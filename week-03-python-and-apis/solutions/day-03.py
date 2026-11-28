"""Week 3, Day 3 solutions: APIs, status codes and pagination.

No network, no key. Everything runs against cove/scripts/fake_rentcast.py.
"""

import json
import pathlib
import sys
from collections import Counter

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "cove" / "scripts"))

import fake_rentcast as api

PATH = "/v1/listings/rental/long-term"
KEY = "demo-key"


# ---------------------------------------------------------------------------
# 1. One request.
api.reset()
r = api.get(PATH, params={"limit": 5, "offset": 0}, headers={"X-Api-Key": KEY})
print(f"1. status {r.status_code}, {len(r.json())} records, "
      f"total available {r.headers['X-Total-Available']}")
# 1. status 200, 5 records, total available 250

# Order matters: status first, then the body. Reversing it is the single most
# common API bug, because a failing server often returns HTML, and
# json.JSONDecodeError sends you looking for a parsing problem you do not have.


# ---------------------------------------------------------------------------
# 2. The four failures.
api.reset()
bad_key = api.get(PATH, params={"limit": 5}, headers={"X-Api-Key": "nope"})
bad_path = api.get("/v1/nope", params={"limit": 5}, headers={"X-Api-Key": KEY})
bad_limit = api.get(PATH, params={"limit": 9999}, headers={"X-Api-Key": KEY})
bad_type = api.get(PATH, params={"limit": "abc"}, headers={"X-Api-Key": KEY})

for label, resp in [("401 bad key", bad_key), ("404 bad path", bad_path),
                    ("400 limit too big", bad_limit), ("400 limit not a number", bad_type)]:
    print(f"2. {label:>24}: {resp.status_code} {resp.json().get('message')}")

# Which would I ever retry: NONE of them.
#
# All four are 4xx, which means the request itself was wrong, and the server
# will give the identical answer every time. Retrying 401 five times burns five
# requests to learn what the first one told you.
#
# The only retryable 4xx is 429, because it explicitly means "the request was
# fine, you were just too fast". Everything else in the 400s is a bug in your
# code or your configuration, and the correct response is to stop and fix it.
#
# The 5xx family is the opposite: the request was probably fine and the server
# failed. Those are worth retrying with a growing wait.
#
# One sentence to remember: 4xx is mine, 5xx is theirs, 429 is mine but
# temporary.


# ---------------------------------------------------------------------------
# 3. What each call costs.
api.reset()
print(f"3. start:        {api.usage()}")
api.get(PATH, params={"limit": 5}, headers={"X-Api-Key": "nope"})
print(f"3. after a 401:  {api.usage()}")
api.get(PATH, params={"limit": 5}, headers={"X-Api-Key": KEY})
print(f"3. after a 200:  {api.usage()}")
# 3. start:        {'used': 0, 'limit': 50, 'remaining': 50}
# 3. after a 401:  {'used': 0, 'limit': 50, 'remaining': 50}
# 3. after a 200:  {'used': 1, 'limit': 50, 'remaining': 49}

# Auth is checked before the meter runs, so a wrong key is free. That is this
# API's choice and a reasonable one. Do NOT assume it of a real vendor: some
# bill failed authentication, and some count a 429 against you (ours does).
# Read the docs, and when the docs are silent, measure it with 3 calls before
# you write a loop.


# ---------------------------------------------------------------------------
# 4. Server-side filtering.
api.reset()
totals = {}
for label, params in [
    ("no filter",            {"limit": 1}),
    ("propertyType=Townhome", {"limit": 1, "propertyType": "Townhome"}),
    ("city=Coral Gables",     {"limit": 1, "city": "Coral Gables"}),
    ("status=Inactive",       {"limit": 1, "status": "Inactive"}),
]:
    resp = api.get(PATH, params=params, headers={"X-Api-Key": KEY})
    totals[label] = int(resp.headers["X-Total-Available"])
    print(f"4. {label:>24}: {totals[label]:>4} available")

# 4.                no filter:  250 available
# 4.  propertyType=Townhome:   48 available
# 4.        city=Coral Gables:   21 available
# 4.          status=Inactive:   20 available

# The request arithmetic for collecting just the townhomes:
#
#   Pull everything, filter in Python:
#     250 records / 100 per page = 3 requests, then discard 202 records.
#
#   Pass propertyType=Townhome:
#     48 records fit in 1 page of 100 = 1 REQUEST.
#
# 1 request instead of 3. On a 50 request monthly budget that is the difference
# between 16 pulls a month and 50.
#
# At production scale it is starker. Cove has 7,199 listings and about 1,600
# townhomes. Unfiltered at 500 per page that is 15 requests; filtered it is 4.
# Cove's documented pull strategy ("townhomes first, then houses") exists for
# exactly this reason.
#
# The general principle, which you met in week 1 and will meet again tomorrow:
# filter as close to the data as possible. In SQL that is a WHERE clause rather
# than filtering in Python. Here it is a query parameter rather than a list
# comprehension. Same idea, different layer.


# ---------------------------------------------------------------------------
# 5. fetch_all, at three page sizes.
def fetch_all(key, page_size=100, max_requests=10, verbose=True):
    """Every record, paging until a short page.

    Returns (rows, requests_made).

    max_requests is a HARD guard, not advice. A paging bug (an offset that
    never increments, an inverted condition) is an infinite loop that spends a
    monthly quota in seconds. The guard turns that into an error message.
    """
    headers = {"X-Api-Key": key}
    rows = []
    offset = 0
    made = 0

    while True:
        if made >= max_requests:
            raise SystemExit(
                f"budget guard: stopped after {max_requests} requests "
                f"with {len(rows)} rows collected at offset {offset}"
            )

        resp = api.get(PATH, params={"limit": page_size, "offset": offset},
                       headers=headers)
        made += 1

        if resp.status_code != 200:
            raise SystemExit(f"HTTP {resp.status_code} at offset {offset}: "
                             f"{resp.text[:120]}")

        page = resp.json()
        rows.extend(page)
        if verbose:
            print(f"      offset {offset:>4}: {len(page):>3} records "
                  f"(running total {len(rows)})")

        if len(page) < page_size:
            break

        offset += page_size

    return rows, made


for size in (100, 50):
    api.reset()
    rows, made = fetch_all(KEY, page_size=size, max_requests=20)
    print(f"5. page_size {size:>3}: {len(rows)} records in {made} requests")

# 5. page_size 100: 250 records in 3 requests
# 5. page_size  50: 250 records in 6 requests
#
# 250 at 50 per page is 5 EXACT pages, so no page is ever short and the loop
# cannot tell it is finished. It makes a 6th request, gets 0 records, that page
# is short, and it stops. Twice the requests for the same data.
#
# Page size is a budget decision. Use the largest the API allows.

api.reset()
too_big = api.get(PATH, params={"limit": 250}, headers={"X-Api-Key": KEY})
print(f"5. page_size 250: HTTP {too_big.status_code}, "
      f"{too_big.json().get('message')}")
# 5. page_size 250: HTTP 400, limit must be between 1 and 100
#
# And note that fetch_all would raise SystemExit on this rather than loop, which
# is the behaviour you want: a 400 is permanent, so stopping is correct.


# ---------------------------------------------------------------------------
# 6. The budget guard firing.
api.reset()
try:
    fetch_all(KEY, page_size=100, max_requests=2, verbose=False)
except SystemExit as e:
    print(f"6. guard fired: {e}")
# 6. guard fired: budget guard: stopped after 2 requests with 200 rows
#    collected at offset 200

# It stopped with a message naming the limit, the rows collected and the offset
# reached. All three matter when you are deciding whether to resume or
# investigate.
#
# Without the guard, a bug like forgetting "offset += page_size" would request
# offset 0 forever, at one request per iteration, until the quota was gone. The
# guard costs 3 lines and caps the worst case.


# ---------------------------------------------------------------------------
# 7. Paging with the total, so no wasted request.
def fetch_all_with_total(key, page_size=50, max_requests=20):
    """Page using X-Total-Available, so an exact multiple costs no extra request."""
    headers = {"X-Api-Key": key}

    first = api.get(PATH, params={"limit": page_size, "offset": 0}, headers=headers)
    made = 1
    if first.status_code != 200:
        raise SystemExit(f"HTTP {first.status_code}: {first.text[:120]}")

    rows = list(first.json())
    total = int(first.headers.get("X-Total-Available", len(rows)))

    # -(-a // b) is integer ceiling division: how many pages for `total` rows.
    pages_needed = -(-total // page_size)
    print(f"      total {total}, page size {page_size}, "
          f"{pages_needed} pages needed")

    for page_no in range(1, pages_needed):
        if made >= max_requests:
            raise SystemExit(f"budget guard at {max_requests} requests")
        resp = api.get(PATH,
                       params={"limit": page_size, "offset": page_no * page_size},
                       headers=headers)
        made += 1
        if resp.status_code != 200:
            raise SystemExit(f"HTTP {resp.status_code} on page {page_no}")
        rows.extend(resp.json())

    return rows, made


api.reset()
rows, made = fetch_all_with_total(KEY, page_size=50)
print(f"7. {len(rows)} records in {made} requests (short-page version took 6)")
# 7. 250 records in 5 requests (short-page version took 6)

# One request saved, which is 2% of the monthly budget for one line of
# arithmetic.
#
# -(-total // page_size) is the ceiling-division idiom. 250/50 is exactly 5;
# 251/50 would be 6. math.ceil(total / page_size) reads better and is identical
# in effect, so use whichever your reader will understand faster.
#
# WHEN NOT TO DO THIS: if the total can change between requests (a busy
# marketplace), a count taken on page 1 is already stale by page 5, and you can
# miss records at the end. The short-page version is self-correcting; this
# version trusts a number. For a listings API refreshed twice a month, trusting
# it is fine. For an event stream, it is not. Say which you chose and why.


# ---------------------------------------------------------------------------
# 8. Retries that cost quota.
def get_with_retry(path, params, headers, max_attempts=3, sleep=None):
    """GET with retries for 429 and 5xx only. Never retries another 4xx.

    sleep is injected so tests can pass a no-op. Production passes time.sleep.
    """
    if sleep is None:
        import time
        sleep = time.sleep

    resp = None
    for attempt in range(1, max_attempts + 1):
        resp = api.get(path, params=params, headers=headers)

        if resp.status_code == 200:
            return resp

        if resp.status_code == 429:
            wait = int(resp.headers.get("Retry-After", 2)) * attempt
            print(f"      429 attempt {attempt}/{max_attempts}, waiting {wait}s")
            sleep(wait)
            continue

        if resp.status_code >= 500:
            wait = 2 ** attempt
            print(f"      {resp.status_code} attempt {attempt}/{max_attempts}, "
                  f"waiting {wait}s")
            sleep(wait)
            continue

        return resp      # any other 4xx: permanent, give up now

    return resp


api.reset(force_429_every=3)
successes = 0
for i in range(1, 6):
    resp = get_with_retry(PATH, {"limit": 10}, {"X-Api-Key": KEY},
                          sleep=lambda s: None)
    if resp.status_code == 200:
        successes += 1
    print(f"8. call {i}: {resp.status_code}, quota used {api.usage()['used']}")

print(f"8. {successes} successful calls cost {api.usage()['used']} requests")
# 5 successful calls cost 7 requests.

# That ratio is the lesson. The retries worked: every call eventually returned
# 200. But 5 logical calls consumed 7 of the 50 monthly requests, because this
# API counts a 429 against you.
#
# So retry logic is not free, and "just retry a few times" is a budget
# decision. With max_attempts=5 instead of 3, a persistently rate-limited
# endpoint could spend the whole quota while appearing to work.
#
# Two things that follow:
#   Cap attempts low (3 is usually right) and log every retry, so the cost is
#   visible in the pull log rather than invisible in the bill.
#   Back off exponentially (2, 4, 8) rather than retrying immediately, so an
#   overloaded server gets room instead of more load.
#
# The injected sleep is worth copying as a habit: a retry function with a
# hardcoded time.sleep cannot be tested without actually waiting, so nobody
# tests it, so the retry path is the least-tested and most important code in
# the loader.


# ---------------------------------------------------------------------------
# 9. The budget check.
def check_budget(planned):
    """Refuse to start when the month's remaining quota cannot cover the plan."""
    usage = api.usage()
    if usage["remaining"] < planned:
        raise SystemExit(
            f"need {planned} requests, only {usage['remaining']} left "
            f"of {usage['limit']} this month. Not starting."
        )
    print(f"9. budget ok: planning {planned} of {usage['remaining']} remaining")
    return usage


api.reset()
check_budget(6)

# Now burn almost everything and prove it refuses.
api.reset()
for _ in range(47):
    api.get(PATH, params={"limit": 1}, headers={"X-Api-Key": KEY})
try:
    check_budget(6)
except SystemExit as e:
    print(f"9. refused: {e}")
# 9. refused: need 6 requests, only 3 left of 50 this month. Not starting.

# Three lines, and they turn "we cannot refresh the listings until the 1st"
# into "the script told me not to run it".
#
# Why PLANNED should include headroom: 3 requests for the pages, 1 for a
# possible empty final page, and 2 for retries. 6, not 3. A budget check that
# only covers the happy path passes and then the pull dies halfway.
#
# In production the counter lives in a file (data/rentcast_usage.json) or in
# the rentcast_pulls table, because it has to survive between runs. Here the
# fake API holds it in memory for the length of one script.


# ---------------------------------------------------------------------------
# 10. The deliverable.
VALID_PROPERTY_TYPES = ("House", "Townhome", "Villa")


def reject_reason(raw):
    """Why this record cannot be loaded, or None. Mirrors the DB constraints."""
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


def pull_and_report(key, page_size=100, planned_requests=6):
    """Check the budget, page with a guard, clean, and return a pull log dict.

    The returned dict is one row of rentcast_pulls. Friday writes it to the
    database; today it is printed.
    """
    check_budget(planned_requests)

    rows, made = fetch_all(key, page_size=page_size,
                           max_requests=planned_requests, verbose=False)

    seen_ids = [r.get("id") for r in rows]
    duplicates = len(seen_ids) - len(set(seen_ids))

    reasons = Counter(reject_reason(r) for r in rows)
    loadable = reasons.pop(None, 0)
    rejected = sum(reasons.values())

    assert loadable + rejected == len(rows), "rows do not reconcile"

    notes_parts = []
    if rejected:
        notes_parts.append(
            f"{rejected} rejected: "
            + ", ".join(f"{n} {why}" for why, n in reasons.most_common())
        )
    if duplicates:
        notes_parts.append(f"{duplicates} duplicate ids")
    if not notes_parts:
        notes_parts.append("clean pull, nothing rejected")

    return {
        "endpoint": PATH,
        "params": {"limit": page_size},
        "requests": made,
        "rows_seen": len(rows),
        "rows_loadable": loadable,
        "rows_rejected": rejected,
        "notes": "; ".join(notes_parts),
    }


api.reset()
log = pull_and_report(KEY)
print("10. pull log:")
print(json.dumps(log, indent=2))
# {
#   "endpoint": "/v1/listings/rental/long-term",
#   "params": {"limit": 100},
#   "requests": 3,
#   "rows_seen": 250,
#   "rows_loadable": 232,
#   "rows_rejected": 18,
#   "notes": "18 rejected: 10 property type Condo, 8 no price"
# }

# Why this dict is the deliverable rather than the 232 rows:
#
# The rows are what the business wants. The log is what makes the rows
# trustworthy. Three weeks from now, when a neighborhood count looks wrong, the
# only question that matters is "what did this pull actually contain", and this
# is the only thing that can answer it.
#
# Specifically:
#   requests        proves what the pull cost, so the quota can be managed
#   rows_seen       what the API offered
#   rows_loadable   what we kept
#   rows_rejected   the gap, which must never be invisible
#   notes           WHY, named. "10 Condos" is actionable; "18 rejected" is not
#
# The assert is the same reconciliation habit as week 1's "13 + 104 should have
# been 400". A filter that loses a row without counting it is the most common
# silent failure in data work, and 1 line makes it impossible here.
