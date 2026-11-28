# Week 3, Day 3: APIs, status codes and pagination

**3 hours.** The day the data starts coming from somewhere else.

You need no API key and no network. The repo ships a local stand-in,
`cove/scripts/fake_rentcast.py`, which behaves like the real thing in every way that matters: it
pages, it returns real status codes, it rate-limits you, and it counts your requests against a
50 request monthly quota.

---

## 0:00 to 0:10, Why this matters at Cove

Four facts from Cove's own documentation, all of which are today's lesson:

> RentCast gives up to **500 homes per call** with `limit` and `offset`.
>
> RentCast allows **50 requests a month** on our plan. A full pull costs about **16**.
>
> Always check `data/rentcast_usage.json` **before you pull**.
>
> RentCast only ever talks to your laptop, **because its key is secret**.

Read those together and you can see the shape of the problem. You have a hard budget of 50 requests.
A mistake costs 16 of them. A retry loop with a bug costs all 50 in under a minute, and then nobody
can refresh the listings until next month.

So this is not a lesson about `requests.get`. It is a lesson about spending a scarce resource
carefully, and that is why the fake API counts your requests and shows you the total.

---

## 0:10 to 1:00, Concepts

### What an API actually is

An **API** is a menu of requests a service will accept. An **endpoint** is one item on that menu: a
URL you send a request to.

```
GET https://api.rentcast.io/v1/listings/rental/long-term?limit=100&offset=0
```

| Part | Name | Means |
| --- | --- | --- |
| `GET` | Method | Read something |
| `https://api.rentcast.io` | Host | Which server |
| `/v1/listings/rental/long-term` | Path | Which endpoint |
| `?limit=100&offset=0` | Query parameters | Options, after the `?`, joined by `&` |

### The methods

| Method | Means | Cove uses it for |
| --- | --- | --- |
| `GET` | Read. Changes nothing | Reading listings, reading Supabase |
| `POST` | Create | Quiz answers to the Google Apps Script |
| `PATCH` | Update part of something | Nothing yet |
| `PUT` | Replace entirely | Nothing |
| `DELETE` | Remove | Nothing |

**`GET` is safe to retry. The others are not.** A retried `GET` reads twice, which is harmless. A
retried `POST` may create 2 records. That distinction decides what your retry logic is allowed to do,
and it is why today's retries are only on `GET`.

### The status codes that matter

The number the server returns before anything else. **Check it before you touch the body.**

| Code | Means | What you do |
| --- | --- | --- |
| **200** | OK | Read the body |
| 201 | Created | A `POST` worked |
| 204 | No content | It worked, there is nothing to read |
| **400** | Bad request | **Your** fault. A parameter is wrong. Do not retry, fix the call |
| **401** | Unauthorized | The key is missing or wrong |
| 403 | Forbidden | The key is valid but not allowed to do this |
| **404** | Not found | Wrong path, or the thing does not exist |
| **429** | Too many requests | Slow down. Retry after a wait |
| **500** | Server error | **Their** fault. Retry, carefully |
| 502, 503, 504 | Gateway, unavailable, timeout | Also theirs. Retry |

**The rule that matters: 4xx is your fault, 5xx is theirs.**

- **Never retry a 4xx.** A 401 with the wrong key will be 401 forever, and 5 retries burn 5 requests
  of your 50 to learn nothing. The exception is 429, which is explicitly "try again later".
- **Retry a 5xx**, with a wait, a limit, and a log.

```python
r = api.get(path, params=params, headers=headers)

if r.status_code == 200:
    rows = r.json()
elif r.status_code == 401:
    raise SystemExit("API key is wrong. Check .env, do not retry.")
elif r.status_code == 429:
    ...   # wait and retry
elif r.status_code >= 500:
    ...   # retry
else:
    raise SystemExit(f"unexpected {r.status_code}: {r.text[:200]}")
```

**Gotcha 1: a 200 does not mean you got what you wanted.** It means the request was handled. The body
may be an empty list, or an error object with a `200` wrapper (some APIs genuinely do this). Always
check the shape of what came back, not just the code.

**Gotcha 2: `r.json()` raises if the body is not JSON.** When a server returns an HTML error page with
a 500, `r.json()` gives `json.JSONDecodeError`, and that error is far more confusing than the 500 you
should have checked for first. Check the status code, then parse.

### Headers and keys

**Headers** are extra lines sent with a request. API keys travel in headers, never in the URL,
because URLs get logged.

```python
headers = {"X-Api-Key": key, "Accept": "application/json"}
r = api.get("/v1/listings/rental/long-term", params={"limit": 100}, headers=headers)
```

**The security rule, and this is the one to get right:**

| Key type | Safe in a browser | Why |
| --- | --- | --- |
| RentCast API key | **No. Never** | It is a billing credential. Anyone can read a browser's network traffic |
| Supabase **publishable** (anon) key | Yes | It only grants what row-level security allows |
| Supabase **service_role** key | **No. Never** | It bypasses row-level security entirely |

**Gotcha 3: "in the browser" includes anything a browser downloads.** A key in a `.js` file, in HTML,
in a `config.js`, or in a built bundle is public. Minification is not protection. If a secret key ever
reaches a browser, it is leaked, and the response is to rotate it, not to remove the line.

Keys live in `.env`, which is in `.gitignore`:

```python
import os
from dotenv import load_dotenv

load_dotenv()
key = os.environ.get("RENTCAST_API_KEY")

if not key:
    raise SystemExit("RENTCAST_API_KEY is not set. Copy .env.example to .env.")
```

**Gotcha 4: `.gitignore` only protects files you have not already committed.** Commit `.env` once and
it is in the history forever, even after you delete it. The fix is rotation, not deletion.

### Query parameters, and pushing work to the server

```python
params = {
    "limit": 100,
    "offset": 0,
    "propertyType": "Townhome",
}
```

**Always filter on the server when the API supports it.** Our fake API, like the real one, accepts
`propertyType`, `city` and `status`.

| Approach | Requests to get 48 townhomes |
| --- | --- |
| Pull everything, filter in Python | 3 pages of 100 = 3 requests |
| Pass `propertyType=Townhome` | 1 request |

On a 50 request budget that is a third of your month. The general principle holds everywhere: the
closer the filter is to the data, the less you move. It is the same reason you learned `where` before
you learned pandas.

**Gotcha 5: an unsupported parameter is usually ignored, silently.** You pass `minPrice=2000`, the API
does not support it, you get everything back and assume the filter worked. Always verify a new
parameter by checking the count changed.

### Pagination

Almost no API returns everything at once.

```python
params = {"limit": 100, "offset": 0}     # records 1 to 100
params = {"limit": 100, "offset": 100}   # records 101 to 200
params = {"limit": 100, "offset": 200}   # records 201 to 250, a SHORT page
```

**The loop, and the stopping condition is the whole lesson:**

```python
def fetch_all(key, page_size=100, max_requests=20):
    """Every record, paging until a short page. Never exceeds max_requests."""
    headers = {"X-Api-Key": key}
    all_rows = []
    offset = 0
    requests_made = 0

    while True:
        if requests_made >= max_requests:
            raise SystemExit(f"stopped at {max_requests} requests, budget guard")

        r = api.get("/v1/listings/rental/long-term",
                    params={"limit": page_size, "offset": offset},
                    headers=headers)
        requests_made += 1

        if r.status_code != 200:
            raise SystemExit(f"HTTP {r.status_code} at offset {offset}")

        page = r.json()
        all_rows.extend(page)

        if len(page) < page_size:        # a short page means there is no more
            break

        offset += page_size

    return all_rows, requests_made
```

Four things in there are not optional:

**1. `while True` with a `break`, not a `for` over a guessed page count.** You do not know how many
pages there are until a short one arrives.

**2. The stopping condition is `len(page) < page_size`.** Not "the page is empty". If 250 records
divide into 100 + 100 + 50, the third page is short and you stop having made 3 requests. Stopping only
on an empty page costs you a 4th request to learn nothing, and on a 50 request budget that 4th
request matters.

**Gotcha 6: if the total is an exact multiple of the page size, you DO need the extra empty
request.** 200 records at 100 per page gives 2 full pages, so the loop continues, and the 3rd request
returns an empty page. That is unavoidable with offset paging, and it is why some APIs return a total
count so you can stop earlier. Our fake API sends `X-Total-Available`, and exercise 7 uses it.

**3. `max_requests` is a hard guard.** A paging bug (offset not incrementing, a condition inverted) is
an infinite loop that spends your entire monthly quota in seconds. The guard turns a disaster into an
error message. **Put one in every paging loop you ever write.**

**4. It returns the request count.** You cannot manage a budget you do not measure.

**Gotcha 7: offset paging can skip or duplicate records if the underlying data changes mid-pull.** You
read offset 0 to 99, a new listing is added at the top, and now the record that was at offset 99 is at
100, so you read it twice and miss nothing, or the reverse. On a 3 page pull it is rare. It is also
why yesterday's duplicate check belongs in the loader.

### Rate limiting and retries

A 429 means "you are going too fast". Often with a `Retry-After` header saying how long to wait.

```python
import time

def get_with_retry(path, params, headers, max_attempts=3):
    """GET with retries for 429 and 5xx only. Never retries a 4xx."""
    for attempt in range(1, max_attempts + 1):
        r = api.get(path, params=params, headers=headers)

        if r.status_code == 200:
            return r

        if r.status_code == 429:
            wait = int(r.headers.get("Retry-After", 2)) * attempt
            print(f"429, waiting {wait}s (attempt {attempt}/{max_attempts})")
            time.sleep(wait)
            continue

        if r.status_code >= 500:
            wait = 2 ** attempt                       # 2, 4, 8 seconds
            print(f"{r.status_code}, waiting {wait}s (attempt {attempt}/{max_attempts})")
            time.sleep(wait)
            continue

        # Any other 4xx. Our fault, permanent, do not retry.
        return r

    return r
```

**`2 ** attempt` is exponential backoff: 2, 4, 8 seconds.** Waiting longer each time gives an
overloaded server room to recover. Retrying immediately 3 times makes the problem worse and is how a
client gets blocked.

**Gotcha 8: a retry loop with no attempt limit is a denial of service attack on your own vendor,
written by accident.** Always cap the attempts.

**Gotcha 9: a 429 usually still costs you a request.** Our fake API models it that way, which is the
pessimistic assumption and the right one to code against. So retries are not free, and 3 attempts on
a rate-limited call can cost 3 of your 50.

### Quota arithmetic, done before you pull

```python
print(api.usage())      # {'used': 4, 'limit': 50, 'remaining': 46}
```

Before writing any pull, do the sums:

| | Value |
| --- | --- |
| Monthly limit | 50 |
| Used so far this month | 18 |
| Remaining | 32 |
| Records available | 250 |
| Page size | 100 |
| Requests needed | 3 |
| Plus a possible empty final page | 4 |
| Plus retry headroom | 6 |
| **Safe to proceed** | Yes, 6 of 32 |

**Write that calculation into the script, not into a comment**, so it refuses to run when the budget
is not there:

```python
PLANNED = 6
usage = api.usage()
if usage["remaining"] < PLANNED:
    raise SystemExit(f"need {PLANNED} requests, only {usage['remaining']} left this month")
```

That is 3 lines and it is the difference between a careful pull and an incident.

### Logging the pull

Cove has a table for this (`rentcast_pulls`), and the reason is reconstructability. 3 weeks later,
when a number looks wrong, the question is always "what did the data look like when it was loaded",
and the pull log is the only thing that can answer it.

```python
log = {
    "pulled_at": "...",
    "endpoint": "/v1/listings/rental/long-term",
    "params": {"limit": 100},
    "requests": 3,
    "rows_seen": 250,
    "rows_upserted": 232,
    "notes": "18 rejected: 10 condos, 8 no price",
}
```

`rows_seen` and `rows_upserted` differing by 18, with the reason, is what makes the log useful. Logging
only "success" tells you nothing you could not have guessed.

> **Finish the "How a request becomes a row" artifact today.** 4 lanes: RentCast, your laptop,
> Postgres, the browser. Solid arrows for what runs, dashed for what is not built. Put the key on it:
> show the secret key stopping at your laptop and the publishable key reaching the browser. That one
> detail is the thing you will be asked about in an interview.

---

## 1:00 to 1:45, Walk through

Create `my-answers/w3d3_walkthrough.py`. The `sys.path` line at the top lets you import the fake API
from the scripts folder.

```python
"""Week 3 day 3 walk through. No network, no key required."""

import json
import pathlib
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "cove" / "scripts"))

import fake_rentcast as api

PATH = "/v1/listings/rental/long-term"
KEY = "demo-key"

api.reset()
print("usage at start:", api.usage())

# 1. One request, and the parts of a response
r = api.get(PATH, params={"limit": 5, "offset": 0}, headers={"X-Api-Key": KEY})
print(r)                              # <Response [200]>
print(r.status_code)                  # 200
print(r.ok)                           # True
print(r.headers)                      # a dict, including X-Total-Available
print(len(r.json()))                  # 5
print(r.json()[0]["id"])              # RC-00001

# 2. The header that tells you how much there is
print("total available:", r.headers["X-Total-Available"])   # 250
# Not every API gives you this. When one does, use it.

# 3. A wrong key. Note the code, and note that it costs nothing.
before = api.usage()["used"]
bad = api.get(PATH, params={"limit": 5}, headers={"X-Api-Key": "nope"})
print(bad.status_code, bad.json())                 # 401
print("requests used by the 401:", api.usage()["used"] - before)   # 0
# Auth fails before the meter runs. Retrying a 401 would be pointless AND, on
# a real API that charges for failed auth, expensive.

# 4. A wrong path
print(api.get("/v1/nope", headers={"X-Api-Key": KEY}).status_code)   # 404

# 5. A bad parameter. 400 is YOUR fault. Do not retry.
print(api.get(PATH, params={"limit": 9999}, headers={"X-Api-Key": KEY}).status_code)  # 400
print(api.get(PATH, params={"limit": "abc"}, headers={"X-Api-Key": KEY}).status_code) # 400

# 6. Server-side filtering, and what it saves
r_all = api.get(PATH, params={"limit": 100}, headers={"X-Api-Key": KEY})
r_town = api.get(PATH, params={"limit": 100, "propertyType": "Townhome"},
                 headers={"X-Api-Key": KEY})
print("all available:", r_all.headers["X-Total-Available"])        # 250
print("townhomes available:", r_town.headers["X-Total-Available"]) # 48
# 48 townhomes fit in ONE page of 100. Pulling everything and filtering in
# Python would have cost 3 requests to get the same 48 records.

# 7. The paging loop, written carefully
def fetch_all(key, page_size=100, max_requests=10):
    """Every record, paging until a short page. Returns (rows, requests_made)."""
    headers = {"X-Api-Key": key}
    rows = []
    offset = 0
    made = 0

    while True:
        if made >= max_requests:
            raise SystemExit(f"budget guard: stopped at {max_requests} requests")

        r = api.get(PATH, params={"limit": page_size, "offset": offset},
                    headers=headers)
        made += 1

        if r.status_code != 200:
            raise SystemExit(f"HTTP {r.status_code} at offset {offset}: {r.text[:120]}")

        page = r.json()
        rows.extend(page)
        print(f"  offset {offset:>4}: {len(page):>3} records (total {len(rows)})")

        if len(page) < page_size:
            break

        offset += page_size

    return rows, made

api.reset()
rows, made = fetch_all(KEY)
print(f"{len(rows)} records in {made} requests")
#   offset    0: 100 records (total 100)
#   offset  100: 100 records (total 200)
#   offset  200:  50 records (total 250)
# 250 records in 3 requests

# 8. Gotcha 6: an exact multiple costs an extra request
api.reset()
rows2, made2 = fetch_all(KEY, page_size=50)
print(f"page_size 50: {len(rows2)} records in {made2} requests")
# 250 / 50 = 5 exact pages, so the loop cannot know it is done and makes a
# 6th request that returns nothing. 6 requests instead of 3, for the same data.
# Page size is a budget decision, not a style choice.

# 9. Retries, tested against a server that fails every 3rd request
def get_with_retry(path, params, headers, max_attempts=3, sleep=time.sleep):
    """GET with retries for 429 and 5xx only. Never retries another 4xx."""
    r = None
    for attempt in range(1, max_attempts + 1):
        r = api.get(path, params=params, headers=headers)

        if r.status_code == 200:
            return r
        if r.status_code == 429:
            wait = int(r.headers.get("Retry-After", 2)) * attempt
            print(f"    429 on attempt {attempt}, waiting {wait}s")
            sleep(wait)
            continue
        if r.status_code >= 500:
            wait = 2 ** attempt
            print(f"    {r.status_code} on attempt {attempt}, waiting {wait}s")
            sleep(wait)
            continue
        return r            # another 4xx. Permanent. Give up immediately.
    return r

api.reset(force_429_every=3)
# Pass a no-op sleep so the walk through does not actually wait.
for i in range(1, 6):
    resp = get_with_retry(PATH, {"limit": 10}, {"X-Api-Key": KEY}, sleep=lambda s: None)
    print(f"call {i}: {resp.status_code}, requests used {api.usage()['used']}")
# Every 3rd underlying request 429s, the retry recovers, and the request
# counter shows that the retries COST you. 5 successful calls, more than 5
# requests spent.

# 10. The budget check that goes at the top of a real script
api.reset()
PLANNED = 6
usage = api.usage()
print("usage:", usage)
if usage["remaining"] < PLANNED:
    raise SystemExit(f"need {PLANNED}, only {usage['remaining']} left")
print(f"proceeding: planning {PLANNED} of {usage['remaining']} remaining")

# 11. Put it together with yesterday's cleaning
sys.path.insert(0, str(ROOT / "week-03-python-and-apis" / "solutions"))
rows, made = fetch_all(KEY)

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

from collections import Counter
reasons = Counter(reject_reason(r) for r in rows)
loadable = reasons.pop(None, 0)

log = {
    "endpoint": PATH,
    "params": {"limit": 100},
    "requests": made,
    "rows_seen": len(rows),
    "rows_loadable": loadable,
    "notes": f"{sum(reasons.values())} rejected: "
             + ", ".join(f"{n} {why}" for why, n in reasons.most_common()),
}
print(json.dumps(log, indent=2))
# That dict is one row of rentcast_pulls. Friday writes it to the database.
```

---

## 1:45 to 2:40, Your turn

`week-03-python-and-apis/exercises/day-03.py`.

1. Make one request for 5 records and print the status code, the number of records, and
   `X-Total-Available`. **Expected: 200, 5, 250.**
2. Trigger a 401, a 404 and 2 different 400s. Print each code and the error message. In a comment, say
   which of the 4 you would ever retry, and why.
3. Show that a 401 costs you 0 requests and a successful call costs 1, using `api.usage()`.
4. Compare `X-Total-Available` with no filter against `propertyType=Townhome`, `city=Coral Gables`
   and `status=Inactive`. **Expected: 250, 48, 21, 20.** In a comment, compute how many requests each
   approach would cost to collect just the townhomes.
5. Write `fetch_all(key, page_size, max_requests)` returning `(rows, requests_made)`. Run it at page
   sizes 100, 50 and 250 (which will fail) and record the request count for each. **At 100: 250
   records in 3 requests. At 50: 250 in 6.**
6. Prove the budget guard works: call `fetch_all` with `max_requests=2` and show it stops with a clear
   message rather than looping.
7. Use `X-Total-Available` to page **without** needing a short page to stop. Compute the number of
   requests up front, and show it saves a request at page size 50. **Expected: 5 requests instead of
   6.**
8. Write `get_with_retry` that retries only 429 and 5xx. Test it with `api.reset(force_429_every=3)`
   and show the request counter proving retries cost quota.
9. Write the budget check that refuses to run when fewer than `PLANNED` requests remain. Prove it by
   burning requests first.
10. **The deliverable.** Write `pull_and_report(key)` that: checks the budget, pages with a guard,
    cleans with yesterday's `reject_reason`, and prints a pull log dict with `requests`, `rows_seen`,
    `rows_loadable` and a `notes` string naming every rejection reason.
    **Expected: 3 requests, 250 seen, 232 loadable.**

---

## 2:40 to 2:55, Check yourself

`solutions/day-03.py`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| Called `r.json()` before checking the status | `json.JSONDecodeError` on an HTML error page | Check the code, then parse |
| Retried a 401 | 5 failed attempts, nothing learned | 4xx is your fault and permanent. Only 429 is retryable |
| Retried with no attempt limit | An accidental attack on your vendor | Always cap attempts |
| Retried immediately, 3 times | Made an overloaded server worse | Exponential backoff: 2, 4, 8 |
| No `max_requests` guard | A paging bug spent the monthly quota | Guard every paging loop |
| Stopped only on an empty page | An extra request per pull | Stop on a **short** page |
| Assumed a short page always comes | An infinite loop on an exact multiple | Either accept the extra request or use the total header |
| Pulled everything, filtered in Python | 3 requests instead of 1 | Push filters to the server |
| Passed an unsupported parameter | No filtering, no error | Verify the count changed |
| Put the key in the URL | A credential in every log | Keys go in headers |
| Put the key in client-side code | A leaked billing credential | Secret keys never reach a browser |
| Logged only "success" | Nobody could tell 18 records were dropped | Log rows seen, rows loaded, and why they differ |

### Gotcha review

1. Which status codes do you retry, and which never?
2. Why stop paging on a short page rather than an empty one?
3. When does the short-page rule fail, and what do you do about it?
4. Why does every paging loop need a `max_requests` guard?
5. What does `2 ** attempt` give you over retrying immediately?
6. Which Supabase key is safe in a browser, and which is an incident?
7. Why check the status code before calling `.json()`?
8. You have 32 requests left and need 250 records. What page size, and how many requests?

---

## 2:55 to 3:00, Done when

- [ ] All 10 exercises written and run, answers matching the stated numbers
- [ ] My `fetch_all` has a `max_requests` guard and returns the request count
- [ ] My retry function never retries a 401
- [ ] I can state the 4xx versus 5xx rule in one sentence
- [ ] The "How a request becomes a row" artifact is finished, with the 2 keys marked
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

pandas, and an honest conversation about when it is the wrong tool for something SQL already does
better.
