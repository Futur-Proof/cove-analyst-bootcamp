"""Week 3, Day 2 solutions: lists, dicts, loops and functions."""

import json
import pathlib
from collections import Counter

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent


# ---------------------------------------------------------------------------
# 1. Load all three pages into one list. 250 records.
def load_all_fixtures():
    """Every recorded RentCast record, from all 3 fixture pages."""
    records = []
    for page in (1, 2, 3):
        with open(ROOT / "cove" / "fixtures" / f"rentcast_page_{page}.json") as f:
            records.extend(json.load(f))
    return records


records = load_all_fixtures()
print(f"1. {len(records)} records")          # 250

# .extend() adds every item of one list to another. .append() would have added
# the LIST as a single item, giving 3 records, each of which is a list of 100.
# That is a real and common mistake, and the symptom is len() == 3.


# ---------------------------------------------------------------------------
# 2. The potholes, counted with comprehensions.
no_price = sum(1 for r in records if r.get("price") is None)
no_beds = sum(1 for r in records if r.get("bedrooms") is None)
condos = sum(1 for r in records if r.get("propertyType") == "Condo")
no_office = sum(1 for r in records if r.get("listingOffice") is None)
no_sqft_key = sum(1 for r in records if "squareFootage" not in r)

print(f"2. no price {no_price}, no beds {no_beds}, condos {condos}, "
      f"no office {no_office}, sqft key absent {no_sqft_key}")
# 2. no price 8, no beds 22, condos 10, no office 8, sqft key absent 14

# "sum(1 for ...)" counts without building a list. On 250 records that does not
# matter; on 7,199 it avoids holding a throwaway list in memory, and it reads
# as "count the ones where".
#
# Note the last one uses "not in" rather than .get(): squareFootage is ABSENT
# from 14 records, not null. Those are different facts and only one of them is
# visible to .get().


# ---------------------------------------------------------------------------
# 3. id -> price, skipping records with no price. 242 entries.
price_by_id = {r["id"]: r["price"] for r in records if r.get("price") is not None}
print(f"3. {len(price_by_id)} entries")      # 242

# 250 - 8 = 242. A dict comprehension, and the reason to build one: looking up
# a price by id is now instant, no matter how many records there are. A list
# scan would be O(n) per lookup.
#
# Watch out: if two records shared an id, the second would silently overwrite
# the first and len() would be lower than you expected. Which is exercise 4.


# ---------------------------------------------------------------------------
# 4. Duplicate ids.
id_counts = Counter(r["id"] for r in records)
duplicates = {rid: n for rid, n in id_counts.items() if n > 1}

print(f"4. {len(records)} records, {len(id_counts)} distinct ids, "
      f"{len(duplicates)} duplicated")
# 4. 250 records, 250 distinct ids, 0 duplicated

# What I would do in the loader if duplicates appeared:
#
# 1. COUNT AND LOG IT, always. Even though the upsert would handle it (the
#    primary key means the second write updates the first), the fact that the
#    API sent the same listing twice in one pull is information. It usually
#    means a paging bug: an offset computed wrongly, or the underlying data
#    changing between page requests so a record shifts across the boundary.
#
# 2. DEDUPLICATE BEFORE WRITING, keeping the LAST occurrence. Later pages are
#    more recent reads, so the last copy is the freshest. Keeping the first
#    would preserve a stale price.
#
#        latest = {r["id"]: r for r in records}   # last wins
#        rows = list(latest.values())
#
# 3. DO NOT fail the pull. Duplicates are a quality signal, not a corruption.
#    Load the deduplicated rows, write the count to rentcast_pulls.notes, and
#    investigate the paging separately.
#
# The general rule: a data pipeline should be loud about anomalies and still
# finish. A pipeline that stops on every oddity does not get run, and a
# pipeline that hides them cannot be trusted.


# ---------------------------------------------------------------------------
# 5. price_per_room.
def price_per_room(price, bedrooms):
    """Monthly rent per bedroom, or None when either input is unknown.

    Returns None rather than 0 for an unknown bedroom count, because an
    unknown is not a zero. This mirrors nullif(bedrooms, 0) in the
    homes_for_rent view, so Python and SQL agree.
    """
    if price is None or not bedrooms:
        return None
    return round(price / bedrooms)


for args in [(4175, 3), (4175, 1), (4175, None), (None, 3), (4175, 0), (None, None)]:
    print(f"5. price_per_room{args} = {price_per_room(*args)}")
# (4175, 3)      = 1392
# (4175, 1)      = 4175
# (4175, None)   = None
# (None, 3)      = None
# (4175, 0)      = None
# (None, None)   = None

# "not bedrooms" catches both None and 0, and both mean the same thing here:
# there is no divisor. That shortcut is only safe because 0 bedrooms genuinely
# cannot produce a per-room price. Anywhere a real 0 is meaningful, use
# "bedrooms is None" and handle 0 separately.
#
# round() not int(): int(1391.67) is 1391, and the SQL view rounds. Using int()
# would make Python and SQL disagree by a dollar on most rows, forever.


# ---------------------------------------------------------------------------
# 6. reject_reason.
VALID_PROPERTY_TYPES = ("House", "Townhome", "Villa")


def reject_reason(raw):
    """Why this record cannot be loaded into rental_listings, or None.

    Every reason here mirrors a constraint the database would enforce anyway.
    Checking in Python first means the loader can report "10 condos rejected"
    instead of crashing on a failed insert and losing the batch.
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


reasons = Counter(reject_reason(r) for r in records)
loadable = reasons.pop(None, 0)
print(f"6. {loadable} loadable, {sum(reasons.values())} rejected")
for reason, n in reasons.most_common():
    print(f"      {n:>3}  {reason}")
# 6. 232 loadable, 18 rejected
#       10  property type Condo
#        8  no price

# 232 + 18 = 250. Always check that the parts sum to the whole. It is the same
# habit as week 1 day 2's "13 + 104 does not equal 400", and it catches a
# reject_reason that falls through without returning anything.
#
# Why the reasons mirror the schema: the database has a check constraint on
# property_type and NOT NULL on price. A loader that does not filter first
# gets a failed insert, which in a single transaction aborts the WHOLE batch.
# 7,199 rows lost because 10 of them were condos. Filtering in Python turns
# a batch failure into a line in a report.
#
# Note the f-string in the reason: "property type Condo" rather than just
# "bad property type". When something new appears, say a "Multi-Family", the
# report names it and you learn something. A generic reason tells you nothing.


# ---------------------------------------------------------------------------
# 7. clean_record.
def clean_record(raw):
    """One RentCast record -> one row ready for rental_listings.

    Three things happen here:
      camelCase keys become the snake_case column names,
      every text field is stripped of surrounding whitespace,
      nested objects are read with the (x or {}).get(y) idiom so a null
        nested object produces None instead of raising.

    Assumes reject_reason(raw) returned None, so id, price and propertyType
    are present and valid.
    """
    def text(value):
        """Strip a text field, and turn an empty result into None."""
        if value is None:
            return None
        cleaned = str(value).strip()
        return cleaned or None

    return {
        "id": raw["id"],
        "formatted_address": text(raw.get("formattedAddress")),
        "city": text(raw.get("city")),
        "state": text(raw.get("state")) or "FL",
        "zip_code": text(raw.get("zipCode")),
        "latitude": raw.get("latitude"),
        "longitude": raw.get("longitude"),
        "property_type": raw["propertyType"],
        "bedrooms": raw.get("bedrooms"),
        "bathrooms": raw.get("bathrooms"),
        "square_footage": raw.get("squareFootage"),
        "price": raw["price"],
        "days_on_market": raw.get("daysOnMarket"),
        "listed_date": raw.get("listedDate"),
        "status": text(raw.get("status")) or "Active",
        "listing_office": text((raw.get("listingOffice") or {}).get("name")),
        "mls_number": text(raw.get("mlsNumber")),
        "raw": raw,
    }


sample = clean_record(records[0])
print("7. cleaned record:")
print(json.dumps({k: v for k, v in sample.items() if k != "raw"}, indent=2))

# Decisions worth naming:
#
# The inner text() helper. Written once, applied to every text field. The
# alternative is .strip() repeated 8 times, which is where one gets forgotten.
# A nested function is the right scope for something only this function needs.
#
# "cleaned or None" turns "" into None. An empty string and a missing value are
# the same fact here, and having both in the database means every query needs
# "where x is not null and x <> ''". Normalise at the door.
#
# No "hood" key. The neighborhood tag is assigned by Cove editorially, not by
# RentCast, so the loader must not touch it. If it set hood to None on every
# upsert it would ERASE the editorial tags on all 1,201 tagged homes, every
# pull. That is a one word mistake with a very expensive outcome, and it is the
# reason to think about which columns a loader owns.
#
# "raw": raw keeps the whole payload. The day a column looks wrong, the answer
# is in there. It costs storage and it has paid for itself every time.


# ---------------------------------------------------------------------------
# 8. clean_all.
def clean_all(raw_records):
    """-> (rows, Counter of rejection reasons).

    Returns both the usable rows and an account of everything that was not
    usable. A function that returned only the rows would make silent data loss
    the default behaviour.
    """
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
print(f"8. {len(rows)} rows ready, {sum(problems.values())} rejected "
      f"of {len(records)} received")
for reason, n in problems.most_common():
    print(f"      {n:>3}  {reason}")

assert len(rows) + sum(problems.values()) == len(records), "rows do not reconcile"
print("8. reconciles: rows + rejected == received")

# That assert is 1 line and it is the most valuable line in the file. It makes
# the function incapable of losing a record silently: if a future edit adds a
# "continue" without counting it, the script stops with a clear message
# instead of quietly loading fewer rows.
#
# Put a reconciliation assert in every data function that filters. It is the
# programming equivalent of checking that 13 + 104 should have been 400.


# ---------------------------------------------------------------------------
# 9. The mutable default argument.
def bad_append(row, rows=[]):
    """WRONG. The default list is created once and shared by every call."""
    rows.append(row)
    return rows


print("9. bad: ", bad_append("a"))      # ['a']
print("9. bad: ", bad_append("b"))      # ['a', 'b']
print("9. bad: ", bad_append("c"))      # ['a', 'b', 'c']


def good_append(row, rows=None):
    """Right. A fresh list on every call that does not supply one."""
    if rows is None:
        rows = []
    rows.append(row)
    return rows


print("9. good:", good_append("a"))     # ['a']
print("9. good:", good_append("b"))     # ['b']

# Why the default persists: default arguments are evaluated ONCE, when the
# "def" statement runs, not on each call. So "rows=[]" creates exactly one list
# object, which becomes a permanent attribute of the function, and every call
# that does not pass its own list appends to that same object.
#
# Why it matters in a loader: a function like
#     def collect(record, out=[]):
# used across 3 pages would accumulate page 1's records into pages 2 and 3,
# and you would load 100, then 200, then 300 rows for 250 records. The counts
# would be wrong in a way that looks like a paging bug, and you would spend the
# afternoon in the wrong file.
#
# The rule: a default argument must be immutable. None, a number, a string, or
# a tuple. Never a list, dict or set.


# ---------------------------------------------------------------------------
# 10. to_int.
def to_int(text):
    """Read a number out of messy text. None when it cannot be read.

    Handles currency symbols, thousands separators and surrounding whitespace.
    Deliberately returns None for a decimal string: see the note below.
    """
    if text is None:
        return None
    cleaned = str(text).strip().replace("$", "").replace(",", "")
    if not cleaned:
        return None
    try:
        return int(cleaned)
    except ValueError:
        return None


for t in ("$4,175", " 4175 ", "4175.00", None, "", "four thousand", "-500", "4 175"):
    print(f"10. {t!r:>18} -> {to_int(t)}")
# '$4,175'        -> 4175
# ' 4175 '        -> 4175
# '4175.00'       -> None
# None            -> None
# ''              -> None
# 'four thousand' -> None
# '-500'          -> -500
# '4 175'         -> None

# THE DECISION ABOUT "4175.00", written down:
#
# It returns None, because int("4175.00") raises ValueError. I am keeping that
# behaviour rather than adding a float conversion, deliberately:
#
#   This function reads WHOLE DOLLAR rents. A decimal in a rent field means
#   something unexpected happened upstream: the source changed format, or the
#   field is not the one I think it is, or someone is sending cents. In every
#   one of those cases I would rather the row be rejected and counted than
#   silently converted.
#
#   If I wrote int(float("4175.00")) it would also silently accept "4175.99"
#   and truncate it to 4175, losing 99 cents with no record. On one row that is
#   nothing. Applied to a column it is an unexplainable reconciliation gap.
#
# What I would do if real data turned out to have decimals: add it as an
# explicit, separate branch with a comment saying the source sends decimals and
# we round them, so the next reader knows it was a decision and not an
# accident.
#
# Note "-500" returns -500 and does NOT reject. That is correct for this
# function, whose only job is to read a number. Rejecting a negative rent is
# reject_reason's job, and the database's check constraint is the backstop.
# One function, one responsibility: a to_int that also enforced business rules
# would be unusable anywhere else.
