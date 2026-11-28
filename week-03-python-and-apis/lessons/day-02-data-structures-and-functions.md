# Week 3, Day 2: Lists, dicts, loops and functions

**3 hours.** Yesterday's long-hand loop becomes one line, and you write the functions the loader is
made of.

---

## 0:00 to 0:10, Why this matters at Cove

Yesterday you counted 4 condos on page 1 with a loop and 3 counters. The real loader has to do about
20 of those checks, on 7,199 records, and then produce a clean list ready for the database.

Written as 20 loops with 20 counters, that is 200 lines nobody can review. Written with the right
tools it is about 40 lines, and each one says what it does.

Today's output is the shape of the real thing:

1. **A function that turns one messy API record into one clean database row**, or rejects it with a
   reason.
2. **A function that runs that over a list** and returns the clean rows plus a count of what was
   rejected and why.

That second return value is the part that matters. A loader that silently drops 10 condos and 8
priceless listings is a loader nobody can trust. One that tells you it dropped 18 rows for 2 named
reasons is one you can run on a schedule.

---

## 0:10 to 1:00, Concepts

### Lists

A list is an ordered collection. Excel's column of values.

```python
prices = [4175, 4025, 4325, 3900]

prices[0]            # 4175, the first. Counting starts at 0
prices[-1]           # 3900, the last
prices[0:2]          # [4175, 4025]. End EXCLUDED
len(prices)          # 4
prices.append(5000)  # adds to the end, changes the list in place
sum(prices)          # 21425
min(prices), max(prices)
sorted(prices)       # a NEW sorted list
prices.sort()        # sorts IN PLACE and returns None
4175 in prices       # True
```

**Gotcha 1: `sorted(x)` returns a new list and `x.sort()` returns `None`.** So
`prices = prices.sort()` sets `prices` to `None`, and the error appears much later, somewhere else.
The rule: methods that change a list in place return `None`. `.append()`, `.sort()`, `.reverse()`,
`.extend()` all do.

**Gotcha 2: never modify a list while looping over it.**

```python
for p in prices:
    if p > 4200:
        prices.remove(p)     # skips items, silently
```

Build a new list instead. That is what comprehensions are for.

### Dicts

A dict maps keys to values. One row of data, with named fields. This is how JSON arrives.

```python
listing = {
    "id": "RC-00001",
    "price": 4175,
    "bedrooms": 3,
}

listing["id"]                     # "RC-00001"
listing["hood"]                   # KeyError: 'hood'
listing.get("hood")               # None
listing.get("hood", "untagged")   # "untagged"
listing["hood"] = "kendall"       # adds it
"price" in listing                # True
listing.keys()                    # the field names
listing.values()                  # the values
listing.items()                   # (key, value) pairs
del listing["hood"]               # removes it
```

**`[]` versus `.get()` is the most consequential choice you make when reading API data.**

| | Key present | Key absent |
| --- | --- | --- |
| `d["x"]` | The value | **`KeyError`, the script stops** |
| `d.get("x")` | The value | `None`, the script continues |
| `d.get("x", 0)` | The value | `0` |

**Use `[]` when the key must be there** and its absence means the record is broken. Use `.get()` for
anything optional. For API data that is nearly everything.

**Gotcha 3: `.get()` with a default does not help when the value is present but `None`.**

```python
{"bedrooms": None}.get("bedrooms", 0)      # None, not 0
```

The key **is** there, so the default never fires. If you want 0 for both cases:

```python
beds = record.get("bedrooms") or 0                    # but 0 and "" also become 0
beds = record.get("bedrooms")
beds = 0 if beds is None else beds                    # explicit, and correct
```

### The nested-None idiom, which you will use every day

Yesterday's most dangerous failure:

```python
record["listingOffice"]["name"]
# TypeError: 'NoneType' object is not subscriptable
```

The fix, and it is worth memorising exactly as written:

```python
office = (record.get("listingOffice") or {}).get("name")
```

Read it: get the office; if it is `None` or missing, use an empty dict instead; then get `name` from
whatever you ended up with. Returns `None` cleanly in every failure case, never raises.

For 3 levels deep it composes:

```python
email = ((record.get("listingAgent") or {}).get("contact") or {}).get("email")
```

That is ugly, and it is still better than a `try` block, because it says what the default is at the
point where the default applies.

### Loops

```python
for price in prices:
    print(price)

for i, price in enumerate(prices):
    print(f"{i}: {price}")                  # enumerate gives you the index too

for key, value in listing.items():
    print(f"{key} = {value}")

for n in range(5):
    print(n)                                # 0 1 2 3 4. Stop value EXCLUDED

for a, b in zip(prices, beds_list):
    print(a, b)                             # pairs up two lists
```

**Gotcha 4: `range(5)` is 0 to 4.** Like a slice, the end is excluded. `range(1, 5)` is 1 to 4.

**Gotcha 5: you rarely need `range(len(x))`.** `for i in range(len(prices))` then `prices[i]` is the
mark of someone translating from another language. Iterate the thing directly, or use `enumerate`.

`break` leaves the loop. `continue` skips to the next iteration. `continue` is how a loader skips a
bad row:

```python
for record in records:
    if record.get("price") is None:
        skipped += 1
        continue                            # next record, no further work
    clean.append(transform(record))
```

### Comprehensions, which replace most loops

```python
prices = [r["price"] for r in records if r.get("price") is not None]
```

Read it as: **the list of `r["price"]`, for each `r` in `records`, where the price is not None.**

That one line replaces 5:

```python
prices = []
for r in records:
    if r.get("price") is not None:
        prices.append(r["price"])
```

More shapes you will use:

```python
# Filter only
houses = [r for r in records if r.get("propertyType") == "House"]

# Transform only
ids = [r["id"] for r in records]

# Both, with a calculation
per_room = [round(r["price"] / r["bedrooms"])
            for r in records
            if r.get("price") and r.get("bedrooms")]

# Count without building the list
condos = sum(1 for r in records if r.get("propertyType") == "Condo")

# A dict comprehension: id to price
price_by_id = {r["id"]: r["price"] for r in records if r.get("price")}

# A set, for fast membership tests and deduplication
offices = {(r.get("listingOffice") or {}).get("name") for r in records}
offices.discard(None)
```

**Gotcha 6: a comprehension over 3 lines with 2 conditions and a nested loop is worse than the loop
it replaced.** The threshold is roughly: if it does not fit on one line and read as a sentence, write
the loop. Clever is not the goal.

### Sets, and why they matter for the loader

```python
seen = set()
duplicates = 0

for r in records:
    if r["id"] in seen:
        duplicates += 1
        continue
    seen.add(r["id"])
```

A set holds unique values and membership tests are instant regardless of size. The same code with a
list (`if r["id"] in seen_list`) gets slower with every record, and on 7,199 records that is the
difference between instant and a noticeable wait.

Deduplication in one line:

```python
unique_ids = {r["id"] for r in records}
print(len(records), len(unique_ids))      # if these differ, the API sent duplicates
```

**That check belongs in the real loader.** The database's primary key would catch it, but you want to
know it happened rather than find out from an upsert count.

### Functions

```python
def price_per_room(price, bedrooms):
    """Monthly rent per bedroom, or None when either input is unknown.

    Returns None rather than 0, because an unknown is not a zero.
    """
    if price is None or not bedrooms:
        return None
    return round(price / bedrooms)


print(price_per_room(4175, 3))      # 1392
print(price_per_room(4175, None))   # None
print(price_per_room(None, 3))      # None
print(price_per_room(4175, 0))      # None, because 0 is falsy
```

- `def` defines it, the body is indented, `return` sends a value back.
- A function with no `return` returns `None`.
- The triple-quoted string is the **docstring**. Write one. It is the only documentation that stays
  next to the code.

**Why `not bedrooms` rather than `bedrooms is None`** in that function: it catches both `None` and
`0`, and both mean "cannot divide". That is a deliberate shortcut, and it is only safe because 0
bedrooms genuinely cannot produce a per-room price. In most places prefer the explicit check.

Default arguments:

```python
def band(price, cheap_under=2000, mid_under=4000):
    if price < cheap_under:
        return "cheap"
    if price < mid_under:
        return "mid"
    return "high"

band(3000)                     # "mid"
band(3000, mid_under=2500)     # "high". Named arguments, in any order
```

**Gotcha 7: never use a list or dict as a default argument.**

```python
def add_row(row, rows=[]):      # WRONG
    rows.append(row)
    return rows

add_row("a")     # ['a']
add_row("b")     # ['a', 'b']   <- the SAME list, still there
```

The default is created **once**, when the function is defined, and shared by every call. The fix:

```python
def add_row(row, rows=None):
    if rows is None:
        rows = []
    rows.append(row)
    return rows
```

This is the single most famous Python gotcha and it will bite you once.

### Returning several values

```python
def summarise(records):
    """Return (clean_rows, rejected_counts)."""
    clean = []
    rejected = {}

    for r in records:
        reason = reject_reason(r)
        if reason:
            rejected[reason] = rejected.get(reason, 0) + 1
            continue
        clean.append(r)

    return clean, rejected


rows, problems = summarise(records)
print(f"{len(rows)} clean, {sum(problems.values())} rejected: {problems}")
```

`return a, b` returns a tuple, and `rows, problems = ...` unpacks it. **This is the shape of every
data job you will ever write: the good rows, and an account of what happened to the rest.**

`rejected[reason] = rejected.get(reason, 0) + 1` is the counting idiom. The standard library has a
tidier version:

```python
from collections import Counter

reasons = Counter(reject_reason(r) for r in records if reject_reason(r))
print(reasons)                  # Counter({'condo': 10, 'no price': 8, ...})
print(reasons.most_common(3))
```

`Counter` is worth knowing. It is a dict that counts, and `.most_common()` is a group-by-and-order-by
in one call.

### `try` and `except`

```python
try:
    value = int(text)
except ValueError:
    value = None
```

This is `=IFERROR(...)`, with the important difference that **you name which error you are willing to
handle.**

```python
# WRONG. Hides every bug you have, including the typo on the next line.
try:
    do_everything()
except Exception:
    pass

# Right. Specific error, specific response, and it says what happened.
try:
    rows = json.load(f)
except json.JSONDecodeError as e:
    print(f"the API did not return JSON: {e}")
    rows = []
```

**Gotcha 8: a bare `except:` or `except Exception: pass` is how a loader runs green for a month while
loading nothing.** Catch the specific error you expected, let everything else crash. A crash you can
see beats silence you cannot.

**Gotcha 9: use `try` for things outside your control, and an `if` for things inside it.** A missing
dict key is an `if` (or `.get()`). A network timeout is a `try`. Using `try/except KeyError` where
`.get()` would do is slower and hides intent.

`finally` always runs:

```python
try:
    conn = connect()
    load(conn)
finally:
    conn.close()        # runs whether load() worked or raised
```

### Reading and writing JSON

```python
import json

with open(path) as f:
    records = json.load(f)                 # file -> Python

with open(out_path, "w") as f:
    json.dump(records, f, indent=2)        # Python -> file
```

**Gotcha 10: `json.dump` fails on a `date`, a `Decimal` or a `set`.**

```
TypeError: Object of type date is not JSON serializable
```

Convert first: `str(d)` for a date, `float(d)` for a Decimal, `list(s)` for a set.

**Gotcha 11: writing with `"w"` truncates the file immediately.** If your script then crashes, you
have an empty file and no backup. For anything that matters, write to a temporary name and rename it
when the write succeeded.

### Where the loader is going

By Friday you will have this shape, and today you build the first 2 functions:

```python
def clean_record(raw):
    """One API record -> one database row, or None with a reason."""

def reject_reason(raw):
    """Why this record cannot be loaded, or None if it can."""

def clean_all(raw_records):
    """-> (rows, Counter of rejection reasons)"""

def fetch_all_pages(key):            # day 3
    """-> every record, paging until a short page."""

def upsert(rows, conn):              # day 5
    """Write rows, safe to run twice."""
```

> **Build the "How a request becomes a row" artifact today**, even though you have not written the
> API call yet. 4 lanes: RentCast, your laptop, Postgres, the browser. Put what you have built so far
> on it (the fixtures, `clean_record`), and mark the rest as "not built yet". You will fill it in on
> Wednesday and Friday, and that progression is the point.

---

## 1:00 to 1:45, Walk through

Create `my-answers/w3d2_walkthrough.py`.

```python
"""Week 3 day 2 walk through."""

import json
import pathlib
from collections import Counter

ROOT = pathlib.Path(__file__).resolve().parent.parent

with open(ROOT / "cove" / "fixtures" / "rentcast_page_1.json") as f:
    records = json.load(f)

print(f"{len(records)} records")        # 100

# 1. Lists, and the sort trap
prices = [r["price"] for r in records if r.get("price") is not None]
print(len(prices), min(prices), max(prices))

wrong = prices.sort()
print("prices.sort() returned:", wrong)      # None. Gotcha 1.
print("but the list IS sorted:", prices[:3])

# 2. Comprehensions replacing yesterday's loops
houses = [r for r in records if r.get("propertyType") == "House"]
condos = sum(1 for r in records if r.get("propertyType") == "Condo")
no_price = sum(1 for r in records if r.get("price") is None)
no_beds = sum(1 for r in records if r.get("bedrooms") is None)
print(f"houses {len(houses)}, condos {condos}, no price {no_price}, no beds {no_beds}")
# 4, 3, 9 for the last three. Same answers as yesterday, 3 lines instead of 12.

# 3. The nested-None idiom
offices = []
for r in records:
    offices.append((r.get("listingOffice") or {}).get("name"))

print(f"{sum(1 for o in offices if o is None)} records have no office name")

# Compare with the naive version, which raises:
try:
    _ = [r["listingOffice"]["name"] for r in records]
except TypeError as e:
    print("naive version:", e)

# 4. Counter, which is a group-by in one line
office_counts = Counter(
    (r.get("listingOffice") or {}).get("name") or "unknown"
    for r in records
)
for name, n in office_counts.most_common(5):
    print(f"{n:>4}  {name}")

# 5. Sets, for duplicates
ids = [r["id"] for r in records]
unique = set(ids)
print(f"{len(ids)} records, {len(unique)} unique ids")
# If these ever differ, the API sent you the same listing twice.

# 6. A function with a docstring
def price_per_room(price, bedrooms):
    """Monthly rent per bedroom, or None when either input is unknown."""
    if price is None or not bedrooms:
        return None
    return round(price / bedrooms)

print(price_per_room(4175, 3))      # 1392
print(price_per_room(4175, None))   # None
print(price_per_room(None, 3))      # None
print(price_per_room(4175, 0))      # None

# 7. The mutable default argument trap. Run it and watch.
def bad_append(row, rows=[]):
    rows.append(row)
    return rows

print(bad_append("a"))     # ['a']
print(bad_append("b"))     # ['a', 'b']  <- the same list persisted
print(bad_append("c"))     # ['a', 'b', 'c']

def good_append(row, rows=None):
    if rows is None:
        rows = []
    rows.append(row)
    return rows

print(good_append("a"))    # ['a']
print(good_append("b"))    # ['b']

# 8. reject_reason: the first real loader function
def reject_reason(raw):
    """Why this record cannot be loaded into rental_listings, or None.

    The reasons mirror the database's own constraints, so the loader rejects
    what the schema would reject anyway. Finding out here is cheaper than
    finding out from a failed insert.
    """
    if not raw.get("id"):
        return "no id"
    if raw.get("price") is None:
        return "no price"
    if raw.get("price", 0) <= 0:
        return "price not positive"
    ptype = raw.get("propertyType")
    if ptype not in ("House", "Townhome", "Villa"):
        return f"property type {ptype}"
    return None

reasons = Counter(reject_reason(r) for r in records)
print(reasons)
# Counter({None: 93, 'property type Condo': 4, 'no price': 3})
# 93 loadable, 7 rejected, every rejection named.

# 9. clean_record: the second one
def clean_record(raw):
    """One RentCast record -> one row ready for rental_listings."""
    beds = raw.get("bedrooms")
    return {
        "id": raw["id"],
        "formatted_address": (raw.get("formattedAddress") or "").strip(),
        "city": (raw.get("city") or "").strip(),
        "state": raw.get("state") or "FL",
        "zip_code": (raw.get("zipCode") or "").strip() or None,
        "latitude": raw.get("latitude"),
        "longitude": raw.get("longitude"),
        "property_type": raw["propertyType"],
        "bedrooms": beds,
        "bathrooms": raw.get("bathrooms"),
        "square_footage": raw.get("squareFootage"),
        "price": raw["price"],
        "days_on_market": raw.get("daysOnMarket"),
        "listed_date": raw.get("listedDate"),
        "status": raw.get("status") or "Active",
        "listing_office": (raw.get("listingOffice") or {}).get("name"),
        "mls_number": raw.get("mlsNumber"),
    }

print(json.dumps(clean_record(records[0]), indent=2))
# Note: camelCase in, snake_case out, matching the database's column names.
# Note: .strip() on every text field. Note: no "hood" at all, because the
# neighborhood tag is assigned by Cove, not by RentCast.

# 10. clean_all: the shape of every data job
def clean_all(raw_records):
    """-> (rows, Counter of rejection reasons)."""
    rows = []
    rejected = Counter()

    for raw in raw_records:
        reason = reject_reason(raw)
        if reason:
            rejected[reason] += 1
            continue
        rows.append(clean_record(raw))

    return rows, rejected

rows, problems = clean_all(records)
print(f"{len(rows)} clean rows, {sum(problems.values())} rejected")
for reason, n in problems.most_common():
    print(f"  {n:>3}  {reason}")

# The two return values are the whole point. A loader that returns only the
# clean rows is a loader that silently throws data away.

# 11. try/except, specific
def to_int(text):
    """'$4,175' -> 4175. None when it cannot be read as a number."""
    if text is None:
        return None
    cleaned = str(text).strip().replace("$", "").replace(",", "")
    try:
        return int(cleaned)
    except ValueError:
        return None

for t in ("$4,175", " 4175 ", "4175.00", "four thousand", None, ""):
    print(f"{t!r:>20} -> {to_int(t)}")
# "4175.00" returns None, because int() refuses a decimal string. Whether that
# is right depends on your data. Deciding it, and writing the decision down, is
# the job.

# 12. Write JSON out
out = ROOT / "my-answers" / "clean_page_1.json"
out.parent.mkdir(exist_ok=True)
with open(out, "w") as f:
    json.dump(rows, f, indent=1)
print(f"wrote {len(rows)} rows to {out}")
```

---

## 1:45 to 2:40, Your turn

`week-03-python-and-apis/exercises/day-02.py`.

1. Load **all 3** fixture pages into one list. **Expected: 250 records.**
2. Using comprehensions, count across all 250: records with no price, no bedroom count, `Condo`
   property type, and a `None` listing office. **Expected: 8, 22, 10, 8.**
3. Build a dict mapping `id` to `price`, skipping records with no price. **Expected: 242 entries.**
4. Check for duplicate ids across all 250 records and report the count of each. In a comment, say
   what you would do in the loader if duplicates appeared.
5. Write `price_per_room(price, bedrooms)` with a docstring, returning `None` when either is unknown.
   Test it with 6 inputs including `0` and `None`.
6. Write `reject_reason(raw)` returning a string or `None`, mirroring the database's constraints.
   Run it over all 250 and print a `Counter`. **Expected: 232 loadable, 10 condos, 8 with no price.**
7. Write `clean_record(raw)` producing snake_case keys matching `rental_listings`, stripping
   whitespace from every text field, and using the nested-None idiom for the office name.
8. Write `clean_all(records)` returning `(rows, Counter)`. Print a summary of 1 line plus 1 line per
   rejection reason.
9. **The trap.** Write a function with a mutable default argument, call it 3 times, and show the bug.
   Then fix it. In a comment, explain why the default persists.
10. Write `to_int(text)` handling `"$4,175"`, `" 4175 "`, `"4175.00"`, `None`, `""` and
    `"four thousand"`. Make a deliberate decision about `"4175.00"` and write it down in a comment.

---

## 2:40 to 2:55, Check yourself

`solutions/day-02.py`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| `prices = prices.sort()` | `prices` became `None` | In-place methods return `None`. Use `sorted()` |
| Removed items while looping | Items silently skipped | Build a new list with a comprehension |
| `record["listingOffice"]["name"]` | `TypeError: 'NoneType' object is not subscriptable` | Use `(d.get("x") or {}).get("y")` |
| `.get("bedrooms", 0)` on a null value | `None`, not 0 | The key exists, so the default never fires |
| `rows=[]` as a default argument | The list grew between calls | Defaults are created once. Use `rows=None` |
| `except Exception: pass` | A loader that loaded nothing, quietly | Catch the specific error. Let the rest crash |
| `try/except KeyError` where `.get()` would do | Slower, and hides intent | `try` for things outside your control |
| `for i in range(len(x))` | Works, reads badly | Iterate the thing, or use `enumerate` |
| `json.dump` on a date | `TypeError: Object of type date is not JSON serializable` | Convert to `str` first |
| Returned only the clean rows | Nobody knew 18 records were dropped | Return the rejection counts too |
| A 4 line comprehension | Nobody could read it | If it does not read as a sentence, write the loop |

### Gotcha review

1. What does `x.sort()` return, and what breaks because of it?
2. Write the nested-None idiom from memory.
3. Why does `.get("bedrooms", 0)` return `None` on `{"bedrooms": None}`?
4. Why is `def f(rows=[])` a bug, and what is the fix?
5. When do you use `try/except` rather than an `if`?
6. Why must `clean_all` return 2 values?
7. What does `Counter` give you that a plain dict does not?
8. Why a set rather than a list for `seen` ids?

---

## 2:55 to 3:00, Done when

- [ ] All 10 exercises written and run by me, answers matching the stated numbers
- [ ] `reject_reason` and `clean_record` work on all 250 records with no exceptions raised
- [ ] I write the nested-None idiom without thinking about it
- [ ] I have seen the mutable default argument bug happen
- [ ] The "How a request becomes a row" artifact exists, with the unbuilt parts marked as unbuilt
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

The API itself. HTTP, headers, keys, the status codes that matter, paging until you run out, and what
to do when the server says 429.
